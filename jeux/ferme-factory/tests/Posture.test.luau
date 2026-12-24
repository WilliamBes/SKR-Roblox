local Posture = require("../src/shared/Posture")

local function point(x: number, y: number, z: number): Posture.Point
	return { X = x, Y = y, Z = z }
end

-- Où arrive le bout du membre plié, depuis son attache
local function tip(haut: Posture.Point, bas: Posture.Point, angle: number): number
	local cos, sin = math.cos(angle), math.sin(angle)
	local x = haut.X + bas.X
	local y = haut.Y + bas.Y * cos - bas.Z * sin
	local z = haut.Z + bas.Y * sin + bas.Z * cos
	return math.sqrt(x * x + y * y + z * z)
end

-- Bras droit, jambe droite, puis un membre aux articulations décalées, comme celui du livreur
for _, limb in { { point(0, -0.73, 0), point(0, -0.91, 0) }, { point(0, -0.82, 0), point(0, -0.93, 0) }, { point(0.12, -0.85, 0), point(0, -0.9, -0.05) } } do
	local haut, bas = limb[1], limb[2]
	for _, distance in { 0.5, 0.9, 1.3, 1.6 } do
		for _, sens in { 1, -1 } do
			local angle = Posture.bend(haut, bas, distance, sens)
			assert(math.abs(tip(haut, bas, angle) - distance) < 1e-6, "le bout tombe à la distance voulue")
			assert(angle * sens > 0, "le coude et le genou plient chacun de leur côté")
		end
	end
	-- Trop loin : tendu ; trop près : plié au plus court, sans erreur de calcul
	assert(math.abs(tip(haut, bas, Posture.bend(haut, bas, 9, 1)) - Posture.reach(haut, bas)) < 0.02, "trop loin, le membre se tend")
	assert(Posture.bend(haut, bas, 0, 1) == Posture.bend(haut, bas, 0, 1), "trop près, l'angle reste un nombre")
end

assert(Posture.bend(point(0, 0, 0), point(0, -1, 0), 1, 1) == 0, "un membre sans longueur ne plie pas")
