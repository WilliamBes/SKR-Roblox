local Relief = require("../src/shared/Relief")

local settings = {
	inner = 182,
	rim = 262,
	outer = 345,
	height = 85,
	roughness = 14,
	step = 9,
	spurInner = 126,
	spurWidth = 14,
	spurHeight = 24,
	seed = 7,
}

-- Les six usines (carrés de 72 studs, à 110 du centre) restent plates
for i = 0, 5 do
	local angle = i * math.pi / 3
	local ux, uz = math.cos(angle), math.sin(angle)
	for radial = 74, 146, 4 do
		for side = -36, 36, 4 do
			local x = ux * radial - uz * side
			local z = uz * radial + ux * side
			assert(Relief.height(x, z, settings, 6) == 0, "relief dans une usine")
		end
	end
end

assert(Relief.height(0, 0, settings, 6) == 0, "centre plat")
assert(Relief.height(270, 0, settings, 6) >= 54, "falaise haute derrière les usines")
assert(Relief.height(400, 0, settings, 6) == 0, "rien au-delà du terrain")

-- Un éperon rocheux sépare deux usines, à 30 degrés
local spur = Relief.height(math.cos(math.pi / 6) * 170, math.sin(math.pi / 6) * 170, settings, 6)
assert(spur > 10, "éperon entre deux usines")

print("Relief : OK")
