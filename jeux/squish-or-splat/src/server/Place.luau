-- Ce que la place ajoute au décor : la machine à capsules, les trois écrans de classement et le socle du jouet de la semaine.
-- Les textes et ce qui bouge sont dessinés par chaque client (client/Capsules, client/Classements, client/Hebdo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Pieces = require(script.Parent.Decor.Pieces)

local Place = {}

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local NEON, GLASS, FOIL = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Foil
local CANDY = { hex("ff5fa8"), hex("36bdff"), hex("ffd43b"), hex("6be05a"), hex("a45bff"), hex("ff8a2b") }

local function machine(parent: Instance)
	local o = Pieces.new(parent, "MachineCapsules", Carte.capsules())
	-- Estrade en trois marches douces
	for i, spec in { { 25, 0.5, "8b45ff" }, { 23, 0.8, "fff3fb" }, { 21, 1.1, "ff8fd0" } } do
		Pieces.solid(o:cyl(spec[2], spec[1], CFrame.new(0, spec[2] / 2 - 0.3 + i * 0.01, 0), hex(spec[3])))
	end
	for i = 1, 20 do
		local a = i / 20 * 2 * math.pi
		o:ball(0.9, CFrame.new(math.sin(a) * 11.7, 0.5, math.cos(a) * 11.7), if i % 2 == 0 then hex("ffe14a") else hex("8ff0ff"), NEON)
	end
	-- Socle ventru
	Pieces.solid(o:cyl(1.6, 14, CFrame.new(0, 1.5, 0), hex("5a22c4")))
	Pieces.solid(o:cyl(7, 12.4, CFrame.new(0, 5.4, 0), hex("8b45ff")))
	o:ring(6.2, 1.3, 26, CFrame.new(0, 2.6, 0), { hex("ffd43b") }, FOIL)
	o:ring(6.3, 1.5, 26, CFrame.new(0, 9, 0), { hex("ffd43b") }, FOIL)
	for i = 0, 11 do
		local a = i / 12 * 2 * math.pi
		o:cyl(5.4, 0.7, CFrame.new(math.sin(a) * 6.15, 5.8, math.cos(a) * 6.15), hex(if i % 2 == 0 then "a873ff" else "ff8fd0"))
	end
	-- Façade : visage, molette et bouche
	Pieces.shadow(o:box(Vector3.new(8.4, 6, 1.2), CFrame.new(0, 5.6, -6), hex("ff5fa8")))
	o:box(Vector3.new(7.6, 5.2, 0.3), CFrame.new(0, 5.6, -6.6), hex("ffa3d4"))
	o:face(0.85, CFrame.new(0, 7, -6.9), hex("ff5fa8"))
	o:disc(0.5, 2.5, CFrame.new(2.2, 4.5, -6.9), hex("ffd43b"), FOIL)
	o:disc(0.5, 1.8, CFrame.new(2.2, 4.5, -7.1), WHITE)
	o:box(Vector3.new(2.1, 0.5, 0.5), CFrame.new(2.2, 4.5, -7.4) * CFrame.Angles(0, 0, math.rad(35)), hex("ff3d5e"))
	o:disc(0.5, 3, CFrame.new(-1.5, 4.4, -6.9), hex("5a22c4"))
	o:disc(0.5, 2.3, CFrame.new(-1.5, 4.4, -7), hex("1f0c4a"))
	o:box(Vector3.new(3.2, 0.5, 2), CFrame.new(-1.5, 3, -7.4) * CFrame.Angles(math.rad(-12), 0, 0), hex("ffd43b"), FOIL)
	o:ball(1.5, CFrame.new(-1.5, 3.9, -7.6), hex("3fe0bd"))
	-- Globe plein de capsules
	local globe = o:ball(15, CFrame.new(0, 15.6, 0), hex("d8f4ff"), GLASS)
	globe.Transparency = 0.72
	Pieces.solid(globe)
	globe.CastShadow = false
	local random = Random.new(11)
	for i = 1, 46 do
		local a, r, y = random:NextNumber(0, 2 * math.pi), math.sqrt(random:NextNumber()) * 5.4, random:NextNumber(-5, 0.6)
		r = math.min(r, math.sqrt(math.max(0.5, 6.1 ^ 2 - y * y)))
		local at = CFrame.new(math.sin(a) * r, 15.6 + y, math.cos(a) * r) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
		local color = CANDY[i % #CANDY + 1]
		o:ball(2.3, at, color)
		o:cyl(0.35, 2.42, at, WHITE)
		if i % 3 == 0 then
			o:ball(2.2, at * CFrame.new(0, 0.16, 0), color:Lerp(WHITE, 0.6))
		end
	end
	o:ball(Vector3.new(2, 4, 0.6), CFrame.new(-4.4, 18.6, -5.2) * CFrame.Angles(0, math.rad(40), math.rad(-35)), WHITE).Transparency = 0.35
	-- Chapeau et étoile
	o:cyl(1.2, 9, CFrame.new(0, 22.6, 0), hex("ffd43b"), FOIL)
	o:cyl(1.4, 7.4, CFrame.new(0, 23.7, 0), hex("8b45ff"))
	o:ball(Vector3.new(6.4, 3.6, 6.4), CFrame.new(0, 24.4, 0), hex("ff5fa8"))
	o:star(5.5, CFrame.new(0, 28.6, 0), hex("ffe14a"), NEON)
	o:star(5.5, CFrame.new(0, 28.6, 0.4) * CFrame.Angles(0, math.pi, 0), hex("ffe14a"), NEON)
	-- Deux capsules géantes de chaque côté, avec un visage
	for _, side in { -1, 1 } do
		local at = CFrame.new(side * 9.2, 0.8, 1.5) * CFrame.Angles(0, side * math.rad(-14), side * math.rad(-9))
		local color = if side < 0 then hex("3fe0bd") else hex("ffb52b")
		local egg = o:ball(Vector3.new(5, 6.4, 5), at * CFrame.new(0, 3, 0), color)
		Pieces.solid(egg)
		o:ball(Vector3.new(5.06, 3.6, 5.06), at * CFrame.new(0, 4.5, 0), WHITE)
		o:ring(2.5, 0.6, 18, at * CFrame.new(0, 3.3, 0), { hex("8b45ff") })
		o:face(0.55, at * CFrame.new(0, 2.1, -2.45), hex("ff8fb0"))
	end
end

local FRAMES = { "8b45ff", "ffb52b", "ff3d5e" }
local STATS = { "rebirths", "toys", "splats" }

local function ranking(parent: Instance, index: number)
	local o = Pieces.new(parent, "Classement" .. index, Carte.ranking(index))
	local color = hex(FRAMES[index])
	local light = color:Lerp(WHITE, 0.45)
	Pieces.solid(o:box(Vector3.new(12.4, 1, 4), CFrame.new(0, 0.3, 0), color))
	o:box(Vector3.new(11.4, 0.5, 3.4), CFrame.new(0, 1, 0), light)
	for _, side in { -1, 1 } do
		Pieces.solid(o:cyl(19, 1.2, CFrame.new(side * 5.7, 9.6, 0), WHITE))
		for i = 0, 6 do
			o:cyl(1.2, 1.32, CFrame.new(side * 5.7, 1.8 + i * 2.6, 0), color)
		end
		o:ball(2, CFrame.new(side * 5.7, 19.8, 0), light, NEON)
	end
	Pieces.shadow(o:box(Vector3.new(10.8, 15, 1), CFrame.new(0, 10, 0), color))
	-- L'écran : le client y écrit les noms
	local screen = o:box(Vector3.new(9.8, 14, 0.3), CFrame.new(0, 10, -0.6), hex("2b1650"))
	screen.Name = "Ecran"
	screen:SetAttribute("Stat", STATS[index])
	-- Fronton
	o:ball(Vector3.new(9, 4.4, 1.8), CFrame.new(0, 18.4, 0), color)
	if index == 1 then
		for i = -1, 1 do
			o:cone(3 + (1 - math.abs(i)), 1.8, 0.3, 5, CFrame.new(i * 2.2, 20, 0) * CFrame.Angles(0, 0, i * -0.25), { hex("ffd43b") }, FOIL)
			o:ball(1, CFrame.new(i * 3, 23 + (1 - math.abs(i)) * 1.2, 0), hex("ff5fa8"), NEON)
		end
	elseif index == 2 then
		o:star(5, CFrame.new(0, 22, -0.4), hex("ffe14a"), NEON)
		o:ball(Vector3.new(2.4, 2.4, 0.8), CFrame.new(0, 21.8, -0.5), hex("ffe14a"))
		o:face(0.45, CFrame.new(0, 21.8, -0.9), hex("ff8fb0"))
	else
		-- Jouet en crêpe
		o:ball(Vector3.new(6.4, 2.4, 1.6), CFrame.new(0, 21.4, -0.2), hex("a6ec3f"))
		for i = -2, 2 do
			o:ball(Vector3.new(1.4, 1.2, 1), CFrame.new(i * 1.5, 20.5 - math.abs(i) * 0.1, -0.2), hex("a6ec3f"))
		end
		for _, side in { -1, 1 } do
			for _, tilt in { -45, 45 } do
				o:box(Vector3.new(1.1, 0.26, 0.2), CFrame.new(side * 1.3, 21.7, -1) * CFrame.Angles(0, 0, math.rad(tilt)), Pieces.INK)
			end
		end
	end
end

-- Socle en gâteau, sous une arche d'ampoules. Le jouet, qui change chaque semaine, est posé par le client.
local function weekly(parent: Instance)
	local o = Pieces.new(parent, "SocleSemaine", Carte.week())
	local coral, gold, cream = hex("ff603c"), hex("ffd43b"), hex("fff3fb")
	Pieces.solid(o:cyl(0.9, 12.5, CFrame.new(0, 0.3, 0), hex("5a22c4")))
	Pieces.solid(o:cyl(1.3, 10.8, CFrame.new(0, 1.1, 0), cream))
	Pieces.solid(o:cyl(1.3, 8.6, CFrame.new(0, 2.2, 0), coral))
	o:ring(4.35, 0.5, 20, CFrame.new(0, 2.85, 0), { gold }, FOIL)
	o:cyl(0.3, 6.6, CFrame.new(0, 2.8, 0), cream)
	-- Glaçage qui coule du deuxième étage, perles autour du premier
	for i = 1, 16 do
		local a = i / 16 * 2 * math.pi
		o:ball(Vector3.new(1.3, 0.9 + i % 3 * 0.45, 0.6), CFrame.Angles(0, a, 0) * CFrame.new(0, 1.55, 5.35), CANDY[i % #CANDY + 1])
		o:ball(0.7, CFrame.new(math.sin(a) * 5.95, 0.95, math.cos(a) * 5.95), hex("fff2a8"), NEON)
	end
	-- Arche derrière le jouet : rayée, avec ses ampoules et une étoile au sommet
	for _, side in { -1, 1 } do
		Pieces.solid(o:cyl(1, 2.2, CFrame.new(side * 5.4, 0.9, 1.6), gold))
		for i = 0, 3 do
			o:cyl(1.55, 1.05, CFrame.new(side * 5.4, 2 + i * 1.5, 1.6), if i % 2 == 0 then cream else coral)
		end
	end
	for i = 0, 12 do
		local a = i / 12 * math.pi
		local at = CFrame.new(math.cos(a) * 5.4, 7.2 + math.sin(a) * 5.4, 1.6) * CFrame.Angles(0, 0, a)
		o:cyl(1.55, 1.05, at, if i % 2 == 0 then coral else cream)
		o:ball(0.62, at * CFrame.new(0, 0, -0.65), hex("fff2a8"), NEON)
	end
	o:star(3.6, CFrame.new(0, 13.4, 1), hex("ffe14a"), NEON)
end

function Place.build()
	local folder = Instance.new("Folder")
	folder.Name = "Place"
	machine(folder)
	weekly(folder)
	for i = 1, 3 do
		ranking(folder, i)
	end
	folder.Parent = workspace
end

return Place
