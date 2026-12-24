-- L'eau des asperseurs couvre toutes les cases d'une parcelle et retombe toujours dans son cadre.
local Config = require("../src/shared/Config")
local Irrigation = require("../src/shared/Irrigation")

local o = Config.Irrigation
local heads = Irrigation.asperseurs(Config)
assert(#heads == 8, "huit asperseurs par parcelle")

-- Écart entre deux directions, en degrés, de 0 à 180
local function ecart(a: number, b: number): number
	return math.abs((a - b + 180) % 360 - 180)
end

local size, tile = Config.Field.size, Config.Farm.tile
local edge = size * tile / 2
for index = 1, size * size do
	local x = ((index - 1) % size - (size - 1) / 2) * tile
	local z = ((index - 1) // size - (size - 1) / 2) * tile
	local arrosee = 0
	for _, head in heads do
		local dx, dz = x - head.x, z - head.z
		-- Même convention que turn : 0 vers -Z
		if math.sqrt(dx * dx + dz * dz) <= o.reach and ecart(math.deg(math.atan2(-dx, -dz)), head.turn) <= head.sweep + o.spray then
			arrosee += 1
		end
	end
	assert(arrosee >= 1, `case {index} jamais arrosée`)
end

for i, head in heads do
	assert(math.max(math.abs(head.x), math.abs(head.z)) == o.ring, "sur la conduite")
	-- Il va et vient sans dépasser son arc, et part tourné vers les cases
	for seconds = 0, o.period, 0.25 do
		local angle = Irrigation.angle(Config, head, seconds, 0)
		assert(ecart(angle, head.turn) <= head.sweep + 1e-6, "dépasse son arc")
		local a = math.rad(angle)
		-- Le jet entre dans la parcelle : un stud plus loin, il est plus près du milieu
		local x, z = head.x - math.sin(a), head.z - math.cos(a)
		assert(math.max(math.abs(x), math.abs(z)) <= o.ring + 1e-6, `asperseur {i} vers l'extérieur`)
		-- Et l'eau y reste, planches comprises
		x, z = head.x - math.sin(a) * o.reach, head.z - math.cos(a) * o.reach
		assert(math.max(math.abs(x), math.abs(z)) <= edge + 1.3, `asperseur {i} : l'eau dépasse de la parcelle`)
	end
end

-- Le matériel tient entre les cases et le cadre de planches
assert(o.ring - 0.4 > edge - 0.2 and o.ring + 0.4 < edge + 1.3 + 0.01, "conduite hors de sa bande de terre")

-- L'eau part de la buse et touche le sol à bout de portée
local speed, pitch = Irrigation.jet(Config)
local across, up = speed * math.cos(math.rad(pitch)), speed * math.sin(math.rad(pitch))
assert(math.abs(across * o.flight - o.reach) < 1e-6, "portée du jet")
assert(math.abs(o.head + up * o.flight - o.gravity * o.flight ^ 2 / 2) < 1e-6, "le jet touche le sol")
assert(pitch > 5 and pitch < 50, `jet incliné de {pitch} degrés`)
print("ok", string.format("jet à %.0f studs/s, incliné de %.0f degrés, monte à %.1f studs", speed, pitch, o.head + up * up / 2 / o.gravity))
