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
	local look = if kind == "golden" then "F" elseif kind == "jelly" then "G" else nil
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
	end
	return o
end

return ModeleBloc
