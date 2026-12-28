-- Un bloc surprise : cube mou à point d'interrogation, dont la couleur dit la famille et l'ornement le genre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Pate = require(script.Parent.Pate)

local ModeleBloc = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Environ 4 studs de côté, posé sur y = 0
function ModeleBloc.build(kind: string, family: number): any
	local info = Config.Blocks[kind]
	local color = rgb(info.color)
	local second = rgb(Jouets.Families[family].color)
	local white = Color3.new(1, 1, 1)
	local o: any = Pate.new("Bloc")
	local look = if kind == "golden" then "F" elseif kind == "jelly" then "G" elseif kind == "iron" then "M" else nil
	o:rbox(0, 2, 0, 4, 4, 3.6, 0.9, color, look)
	o:rbox(0, 2, 0, 3.4, 3.4, 4.0, 0.8, color:Lerp(white, 0.18), look)
	if kind == "jelly" then
		o:ball(0, 2, 0, 2.2, 2.2, 2.2, "d9ff6b", 0, 0, 0, "N")
	end
	-- Coussinets de la famille aux quatre coins
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			o:ball(x * 1.55, 2 + y * 1.55, -1.6, 1.0, 1.0, 0.7, second)
		end
		o:ball(x * 2.0, 2, 0, 0.7, 2.2, 2.2, second)
	end
	-- Point d'interrogation en relief
	for i = 0, 6 do
		local a = math.rad(-80 + i * 42)
		o:ball(-math.sin(a) * 0.62, 2.55 + math.cos(a) * 0.62, -2.05, 0.5, 0.5, 0.4, white)
	end
	o:ball(0, 1.65, -2.05, 0.48, 0.7, 0.4, white)
	o:ball(0, 0.95, -2.05, 0.55, 0.55, 0.4, white)
	if kind == "jumbo" then
		o:cone(0, 3.9, 0, 2.4, 1.5, "ffe14a", 0, 0, 0, "N", 5)
	elseif kind == "golden" then
		o:crown(4.1, 1.1, "ffcf3d", "ff3d7f")
	elseif kind == "party" then
		o:cone(0, 3.9, 0, 2.2, 2.4, "ff3da5", 0, 0, 0, nil, 7)
		o:ball(0, 6.4, 0, 0.9, 0.9, 0.9, "ffe14a", 0, 0, 0, "N")
	elseif kind == "rich" then
		o:ball(0, 4.3, 0, 1.3, 1.6, 1.3, "7df3ff", 0, 0, 0, "N")
	elseif kind == "bubble" then
		for i, p in { { -0.9, 4.1, 0.9 }, { 0.5, 4.3, 1.2 }, { 1.4, 4.0, 0.6 } } do
			o:ball(p[1], p[2], (i - 2) * 0.5, p[3], p[3], p[3], "e6fbff", 0, 0, 0, "G")
		end
	elseif kind == "twin" then
		-- Deux petites têtes identiques
		for _, x in { -0.95, 0.95 } do
			o:ball(x, 4.5, 0, 1.7, 1.6, 1.6, "ffe14a")
			o:ball(x, 5.45, 0, 0.35, 0.5, 0.35, color)
			for _, eye in { -0.3, 0.3 } do
				o:ball(x + eye, 4.6, -0.72, 0.26, 0.36, 0.2, "2b1650")
			end
			o:ball(x, 4.3, -0.76, 0.34, 0.16, 0.16, "ff5f6f")
		end
	elseif kind == "prism" then
		-- Un arc-en-ciel, et un éclat à chaque pied
		for band, tone in { "ff5f6f", "ffc83d", "5ee06a", "4ab8ff" } do
			local radius = 1.95 - (band - 1) * 0.36
			for i = 0, 10 do
				local a = math.rad(i * 18)
				o:ball(math.cos(a) * radius, 3.95 + math.sin(a) * radius, 0, 0.5, 0.5, 0.7, tone, 0, 0, 0, "N")
			end
		end
		o:star(-1.75, 4.15, -0.6, 0.9, "ffffff", "N")
		o:star(1.75, 4.15, -0.6, 0.9, "ffffff", "N")
	elseif kind == "iron" then
		-- Ceinturé, riveté et cadenassé
		for _, y in { 0.65, 3.35 } do
			o:box(0, y, 0, 4.15, 0.42, 4.15, "5d6a86", 0, 0, 0, "M")
			for i = -1, 1 do
				o:ball(i * 1.0, y, -2.12, 0.34, 0.34, 0.24, "dfe6f2", 0, 0, 0, "M")
			end
		end
		o:rbox(0, 4.55, 0, 1.7, 1.2, 0.8, 0.25, "ffcf3d")
		o:ball(0, 4.55, -0.45, 0.36, 0.46, 0.2, "6b4500")
		for i = 0, 6 do
			local a = math.rad(i * 30)
			o:ball(math.cos(a) * 0.55, 5.15 + math.sin(a) * 0.7, 0, 0.34, 0.34, 0.34, "dfe6f2", 0, 0, 0, "M")
		end
	elseif kind == "meteor" then
		-- Rocher en feu
		o:ball(0, 4.6, 0, 2.1, 1.9, 2, "5b3a3a")
		for _, p in { { -0.5, 4.8, -0.75, 0.6 }, { 0.45, 4.3, -0.85, 0.45 }, { 0.3, 5.1, -0.6, 0.35 } } do
			o:ball(p[1], p[2], p[3], p[4], p[4], 0.35, "3a2226")
		end
		for i, p in { { -0.7, 5.2, 0.3 }, { 0.1, 5.4, 0.35 }, { 0.8, 5.1, 0.3 } } do
			o:cone(p[1], p[2], p[3], 0.9, 1.5 + i % 2 * 0.5, if i == 2 then "ffd43b" else "ff7a12", 0, 0, 0, "N", 4)
		end
	elseif kind == "royal" then
		o:crown(4.1, 1.25, "ffe9a8", "35e0ff")
		-- Col de fourrure et son agrafe
		for i = -3, 3 do
			o:ball(i * 0.62, 3.75, -1.95, 0.7, 0.5, 0.45, white)
		end
		o:ball(0, 3.7, -2.2, 0.62, 0.62, 0.35, "ffcf3d")
		o:ball(0, 3.7, -2.36, 0.36, 0.36, 0.25, "35e0ff", 0, 0, 0, "N")
	elseif kind == "galaxy" then
		-- Planète à anneau, et étoiles sur le cube
		o:ball(0, 5.0, 0, 1.6, 1.6, 1.6, "8f7bff", 0, 0, 0, "N")
		o:ring(0, 5.0, 0, 1.35, 0.22, "7df3ff", 18, 0, 14, "N")
		for _, p in { { -1.3, 3.3, 0.5 }, { 1.35, 2.7, 0.35 }, { -1.4, 1.5, 0.35 }, { 1.2, 0.8, 0.5 } } do
			o:star(p[1], p[2], -2.05, p[3], "ffffff", "N")
		end
	end
	return o
end

return ModeleBloc
