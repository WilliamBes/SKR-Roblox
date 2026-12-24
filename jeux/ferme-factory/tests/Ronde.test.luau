local Config = require("../src/shared/Config")
local Ronde = require("../src/shared/Ronde")

local ducks = Config.Wildlife.ducks
local loop = Ronde.new(ducks.loop)
assert(loop.length > 30 and loop.length < 80, "une ronde de taille normale : " .. loop.length)

-- La boucle passe par chaque point, se referme, avance sans saut et n'a pas de virage brusque
for _, spot in ducks.loop do
	local best = math.huge
	for d = 0, loop.length, 0.05 do
		local x, z = Ronde.at(loop, d)
		best = math.min(best, math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2))
	end
	assert(best < 0.1, "la ronde passe par chaque point")
end
local px, pz, pdx, pdz = Ronde.at(loop, -0.1)
for d = 0, loop.length * 2, 0.1 do
	local x, z, dx, dz = Ronde.at(loop, d)
	assert(math.abs(math.sqrt((x - px) ^ 2 + (z - pz) ^ 2) - 0.1) < 0.02, "un pas régulier, même au bout de la boucle")
	assert(dx * pdx + dz * pdz > 0.75, "pas de virage brusque")
	assert(math.abs(dx * dx + dz * dz - 1) < 1e-6, "une direction de longueur 1")
	px, pz, pdx, pdz = x, z, dx, dz
end

-- Dans l'eau, loin du bord, du ponton, du bouchon de pêche et de la maison des canards
local deck, raft, bob = ducks.deck, ducks.raft, ducks.bob
local function clear(where: string, x: number, z: number, room: number)
	assert((x / (ducks.pond[1] * 0.92)) ^ 2 + (z / (ducks.pond[2] * 0.92)) ^ 2 < 1, where .. " : trop près du bord")
	assert(math.abs(x) > deck[1] + room or z > deck[3] + room, where .. " : sur le ponton")
	assert(math.abs(x - raft[1]) > 1.7 + room or math.abs(z - raft[2]) > 2 + room, where .. " : sur la maison")
	assert((x - bob[1]) ^ 2 + (z - bob[2]) ^ 2 > (0.6 + room) ^ 2, where .. " : sur le bouchon")
end
for d = 0, loop.length, 0.25 do
	local x, z = Ronde.at(loop, d)
	clear("la ronde", x, z, 0.6)
end
clear("le nid", ducks.nest[1], ducks.nest[2], 0.6)
for i, spot in Config.Wildlife.fish.spots do
	-- Il saute vers l'avant, comme tout ce qui regarde vers -Z
	local a = math.rad(spot[3])
	for _, along in { 0, Config.Wildlife.fish.reach } do
		clear("le poisson " .. i, spot[1] - math.sin(a) * along, spot[2] - math.cos(a) * along, 0.4)
	end
end

-- Ils avancent par à-coups, sans jamais reculer
local last, push = Ronde.advance(0, 8, 5, 11)
assert(last == 0 and push == 0, "au départ")
for t = 0.1, 60, 0.1 do
	local d, p = Ronde.advance(t, 8, 5, 11)
	assert(d >= last - 1e-9 and d - last < 11 / 8 * 1.6 * 0.1, "sans reculer ni bondir")
	assert(p >= 0 and p <= 1, "un élan de 0 à 1")
	last = d
end
assert(math.abs(Ronde.advance(13, 8, 5, 11) - 11) < 1e-9 and select(2, Ronde.advance(10, 8, 5, 11)) == 0, "un arrêt entre deux élans")

print("Ronde OK")
